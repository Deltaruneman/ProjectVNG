extends RefCounted
const Mood := preload("chapter_script.gd").Mood
const GIRL := "The Unknown"
const BOOK := "Cổ Thư"
const RULES := preload("ending_rules.gd")
const PROMPTS := {
	"garden_arrival": ["Bữa tối ở Garden", "Bác làm vườn đưa cô bé ổ bánh cuối cùng."],
	"time": ["Chronos   ·   Phút thứ sáu mươi", "Một đứa trẻ vẫn đứng trên cầu trong dấu ấn. Ép lấy sức mạnh sẽ xóa ký ức này."],
	"space": ["Astral   ·   Ba tiếng gõ", "Nếp gấp chỉ mở được một lần. Ở mép giấy có một chiếc lá từ khu rừng của cô bé."],
	"gravity": ["Orbit   ·   Vạch phấn", "Trong ký ức, bàn tay Orbit lại run. Mẩu phấn sắp rơi."],
	"void": ["Void   ·   Chiếc thẻ trống", "Hàng nghìn giọng nói tràn ra từ dấu ấn. Có một người đang đợi được điểm danh."],
	"book_betrayal": ["Một người ở lại", "Nếu nhận giao ước, cô bé sẽ gánh cả ngọn tháp cho tới khi quên tên mình."],
	"judgment": ["Trang cuối của giao ước", "Bốn dấu ấn rơi quanh cuốn sách. Lần này, người cầm bút là cô bé."],
	"name": ["Người thứ năm", "Bốn người giữ tháp đã ký. Dưới dòng cuối, nét chữ của người vẽ đường vẫn còn in hằn."],
}
const MEMORIES := {
	"time": [
		["bridge", "Chronos", "Cháu cứ chạy. Ta giữ kim giây ở đây.", 3],
		["release", GIRL, "Đứa bé qua rồi. Trong tay nó có một mảnh bản đồ.", 3, Mood.HAPPY],
		["release", BOOK, "Nét đầu tiên. Muốn khép vết rách, ta cần đủ cả bốn.", 3, Mood.RESOLUTE],
	],
	"space": [
		["starport", GIRL, "Tôi đứng chờ ở đầu cầu bên kia. Lần này ông cứ đi trước.", 3, Mood.RESOLUTE],
		["starport", "Astral", "Cầm lấy nét chì này. Lần ngược đường cũ, đừng mở đường mới.", 3],
	],
	"gravity": [
		["open_hand", GIRL, "Cháu giữ phấn rồi. Ông buông tay được rồi.", 3, Mood.HAPPY],
		["promise", "Orbit", "Nối hai bờ theo vạch trắng. Ta sẽ giữ chúng cho cháu.", 3],
	],
	"void": [
		["blank_tag", GIRL, "Bên dưới lớp gỉ có một cái tên. Tôi đọc cho ông nghe nhé?", 3],
		["empty_armor", "Void", "…Có mặt.", 3],
		["reverse", BOOK, "Mặt sau chiếc thẻ là nét cuối của bản đồ ngược.", 3, Mood.HAPPY],
	],
}
const CLUES := {
	"time": ["release", "Chronos", "Người ghi danh sách luôn ký bằng hai chữ cái.", 3],
	"space": ["starport", "Astral", "Chữ đầu giống hai mái nhà tựa vào nhau. Chữ A.", 3],
	"gravity": ["promise", "Orbit", "Chữ sau là n. Cậu ta hay kéo nét cuối thành một con đường.", 3],
	"void": ["blank_tag", "Void", "An. Đến lượt ta gọi tên cậu rồi.", 3],
}
const ENDINGS := {
	"guardian": [
		["palm", GIRL, "Tôi đồng ý. Chỉ xin cậu một việc. Đừng đi.", 3, Mood.SAD],
		["guardian", BOOK, "Tôi ở đây. Tôi sẽ nhắc cậu mỗi ngày.", 3, Mood.HAPPY],
		["table", "", "Linh cất bình thuốc. Bác làm vườn dọn bốn chiếc đĩa. Lần này họ được về.", 3],
		["knock_guardian", "", "Hàng nghìn năm sau, một đứa trẻ khác rơi xuống hầm. Cổ Thư gõ ba tiếng.", 3],
		["guardian", BOOK, "Cậu còn nhớ tôi không?", 3, Mood.SAD],
		["guardian", GIRL, "…Cậu là ai?", 3, Mood.SURPRISED],
	],
	"home": [
		["threshold", BOOK, "Nếu cậu đi, mọi người sẽ ra sao?", 3, Mood.WORRIED],
		["escape", GIRL, "Tôi cũng có người đang đợi mình về ăn cơm.", 3, Mood.SAD],
		["knock_escape", "", "Ba tiếng gõ vọng sau lưng. Cô bé bước tiếp.", 3],
		["tear", "", "Trên ngọn cây, trời nứt ra. Cuộc xâm lấn bắt đầu lần nữa.", 3],
	],
	"broken": [
		["confess", BOOK, "Khoan đã! Bản đồ vẫn còn ở trong…", 3, Mood.SURPRISED],
		["ashes", GIRL, "Tôi đã nghe đủ rồi.", 3, Mood.RESOLUTE],
		["knock_ashes", "", "Ba tiếng gõ chìm trong lửa. Phong ấn vỡ. Những gì Void từng nuốt tràn vào Garden.", 3],
		["ashes", "", "Giữa đống tro còn một mảnh giấy. Cô nhận ra con đường dẫn tới cửa nhà mình.", 3],
	],
	"god": [
		["palm", GIRL, "Lần này tôi sẽ bảo vệ mọi người.", 3, Mood.RESOLUTE],
		["guardian", "", "Cô bé giữ bốn thần lực. Không một người nào ở Garden phải chết nữa.", 3],
		["table", "", "Rồi cô khóa mọi cánh cổng. Để không ai già đi, cô giữ kim giây đứng yên.", 3],
		["knock_god", "", "Hàng nghìn năm sau, một lữ khách gõ cửa ba lần.", 3],
		["knock_god", GIRL, "Đứng lại. Ngoài kia nguy hiểm lắm.", 3, Mood.RESOLUTE],
	],
	"loop": [
		["reverse", BOOK, "Thiếu nét rồi. Nếu mở sai đường, chúng sẽ tràn qua.", 3, Mood.WORRIED],
		["bridge", BOOK, "Cho tôi mượn phút cuối, Chronos. Chỉ lần này thôi.", 3, Mood.RESOLUTE],
		["again", BOOK, "Lần sau, đừng ép lấy sức mạnh. Hãy nghe đủ bốn người.", 3, Mood.SAD],
		["knock_again", "", "Ba tiếng gõ. Cô tỉnh dậy trước tấm biển ĐỪNG BƯỚC QUA.", 3],
		["knock_again", GIRL, "…Lại nữa à?", 3, Mood.SURPRISED],
	],
}
const RELEASE := [
	["reverse", GIRL, "Mình có đủ bốn nét rồi. Lần này tôi hỏi cậu trước. Cậu muốn thử không?", 3, Mood.RESOLUTE],
	["confess", BOOK, "Ừ. Đặt tay lên mặt sau nhé. Để tôi tự mở bìa.", 3, Mood.HAPPY],
	["seal", "", "Chronos giữ một phút. Orbit giữ hai bờ. Theo nét chì của Astral, Void trả đoàn quân về bên kia.", 3],
	["table", "", "Vết rách khép lại. Từng cái tên biến mất khỏi giao ước. Không ai còn phải đứng gác.", 3],
	["confess", GIRL, "Cậu có muốn về nhà với tôi không?", 3, Mood.HAPPY],
	["confess", BOOK, "Có.", 3, Mood.HAPPY],
	["confess", GIRL, "Vậy sao cậu còn chưa đi?", 3, Mood.WORRIED],
	["confess", BOOK, "Tôi phải đợi người cuối cùng qua cổng.", 3, Mood.SAD],
	["escape", "", "Cô bé bước qua. Trong tay cô chỉ còn một cuốn sách trắng.", 3],
]


static func response(event: String, answer: String, flags: Dictionary) -> Array:
	if answer == "keep":
		return [["garden", GIRL, "Tôi sẽ để dành. Đường về còn xa lắm.", 3],
			["garden", BOOK, "Nhớ bọc kỹ nhé. Vụn bánh lọt vào gáy sách khó lấy lắm.", 3, Mood.HAPPY]]
	if answer == "rift":
		return [["starport", BOOK, "Cậu vừa nối vết nứt với chiếc lá à? Nó chỉ đủ cho một người.", 3, Mood.SURPRISED],
			["forest_call", GIRL, "Tôi nghe được tiếng gió trong rừng rồi.", 3, Mood.HAPPY]]
	if answer == "power":
		var second := RULES.count(flags.get(RULES.ROUTE, {}), "power") >= 1
		return [["folio", "", "Mực chảy ngược vào lòng bàn tay. Một đoạn ký ức biến mất.", 3],
			["confess", BOOK, "Giờ cả bốn dấu có thể nhập vào người cậu. Đừng làm thế!" if second else "Thêm một lần nữa, các dấu sẽ nhận cậu làm chủ.", 3, Mood.WORRIED]]
	var lines: Array = MEMORIES[event].duplicate()
	if flags.get(RULES.PLUS, false) and "true" in RULES.history(flags):
		lines.append(CLUES[event])
	return lines


static func epilogue(key: String) -> Array:
	if key == "true":
		return RELEASE + [["knock", "", "", 2.8], ["drawing", "", "Không có tiếng đáp. Cô vẽ một căn nhà và cả sáu người ngồi ăn sáng bên nhau.", 3]]
	if key == "secret":
		return RELEASE + [["signature", GIRL, "An. Lần này để tôi đón cậu.", 3, Mood.RESOLUTE],
			["answer", "", "", 3.7], ["signature", BOOK, "Chữ cậu vẫn xấu như ngày nào.", 3, Mood.HAPPY],
			["friends", GIRL, "Về thôi. Mẹ tôi nấu dư một phần đấy.", 3, Mood.HAPPY]]
	return ENDINGS[key]
