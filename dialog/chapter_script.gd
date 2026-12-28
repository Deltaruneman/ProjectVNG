extends RefCounted
## Each row holds the shot, speaker, subtitle and screen time in seconds.
## Consecutive lines in the same shot share the same animation clock.
const GIRL := "The Unknown"
const BOOK := "Cổ Thư"
const KEEPER := "Bác làm vườn"
const SCENES := {
	"basement_executioner_intro": [
		["guard", "Cai ngục", "Ai còn sống thì đáp lời. Còn lại… đứng yên.", 3.55],
	],
	"bringer_of_death_intro": [
		["scythe", GIRL, "Sau lưỡi hái của ông… có cái cán màu đỏ!", 3.3],
	],
	"nightborne_intro": [
		["night", "NightBorne", "Đồng hồ còn chạy. Không ai được đánh thức ông ấy.", 3.8],
	],
	"basement_1_clear": [
		["knock", "", "", 2.45],
		["knock", GIRL, "Cậu gõ hai tiếng. Ai gõ tiếng thứ ba?", 3.25],
		["knock", BOOK, "…Ông ấy vẫn nhớ.", 2.35],
		["ladder", BOOK, "Theo dấu vàng. Cầu thang xuống B2 ở kia.", 3.15],
	],
	"basement_necromancer_intro": [
		["brothers", GIRL, "Khoan… Cậu ấy đang sửa quai mũ cho bạn.", 3.45],
		["dodge", BOOK, "Sang trái!", 1.5],
		["mage", GIRL, "Sao cậu biết ông ấy sẽ đánh về phía đó?", 3.2],
		["mage", BOOK, "Ông ấy thuận tay trái.", 2.35],
		["mage", GIRL, "Tôi còn chẳng nhìn thấy tay ông ấy.", 2.9],
		["mage", BOOK, "Ngày trước thì có.", 2.35],
	],
	"dark_fairy_intro": [
		["fairy", "Dark Fairy", "Đứng yên. Ta sẽ tiễn ngươi.", 2.6],
		["beam", BOOK, "Coi chừng luồng sáng dưới chân!", 2.6],
	],
	"basement_annex_opened": [
		["stone", GIRL, "Cánh cửa này không có tay nắm.", 2.85],
		["stone", BOOK, "Ngày trước, nó chỉ mở từ bên kia.", 3.1],
		["web", BOOK, "Qua mạng nhện là cổng sang Garden. Cầu thang dẫn về khu phụ B2.", 4.6],
	],
	"garden_arrival": [
		["cabbage", KEEPER, "Nhấc chân trái lên, cháu ơi! Cây cải của bác!", 3.65],
		["garden", GIRL, "Cháu ra ngoài rồi à?", 2.35],
		["garden", KEEPER, "Cháu ra vườn rồi.", 2.1],
		["table", GIRL, "Bác chờ ai mà dọn bốn chỗ thế?", 2.85],
		["table", KEEPER, "Bốn người đi giữ tháp. Bác hứa để phần cho họ.", 3.7],
		["still", BOOK, "Người giữ đồng hồ có thể cho ta xem lại đường cậu đến đây.", 4.2],
		["garden", KEEPER, "Nếu qua tháp Thời Gian, tìm giúp bác cái xẻng có vạch đỏ nhé.", 4.35],
		["bread", BOOK, "Cậu vừa kẹp bánh vào giữa hai trang của tôi à?", 3.45],
		["bread", GIRL, "Phần của cậu đấy. Cậu có muốn về nhà với tôi không?", 3.8],
		["bread", BOOK, "Để tôi tìm đường cho cậu trước đã.", 3.25],
	],
	"castle_shovel": [
		["pull", GIRL, "Có vạch đỏ này. Xẻng của bác làm vườn!", 3.1],
		["latch", BOOK, "Cúi xuống!", 1.55],
		["latch", GIRL, "Suýt nữa thì phải trả bác mỗi cái cán.", 3.0],
	],
	"castle_map": [
		["hinge", BOOK, "Ấn viên gạch bên trái. Cửa sẽ mở.", 3.1],
		["blueprint", GIRL, "Sao cậu biết?", 1.9],
		["blueprint", BOOK, "Tôi vẽ những cánh cửa này mà.", 2.85],
		["blueprint", GIRL, "Kể cả cánh cửa không tay nắm dưới hầm à?", 3.45],
	],
	"chronos_arrival": [
		["bridge", "Chronos", "Bốn mươi sáu… Bốn mươi bảy…", 3.1],
		["bridge", "Chronos", "Còn một đứa trẻ trên cầu.", 2.7],
		["reach", GIRL, "Để tôi sang đón.", 2.05],
		["stop", "Chronos", "Đứng lại. Nếu ngươi bước tới, phút này sẽ hết.", 3.85],
	],
	"chronos_ending": [
		["release", "Chronos", "Qua được rồi à?", 2.5],
		["release", GIRL, "Vâng. Ông nghỉ đi.", 2.6],
		["lever", GIRL, "Giữ giúp tôi cái xẻng… Tôi thấy tấm biển rồi!", 3.7],
		["loop", GIRL, "Này! Đừng bước qua đó!", 2.85],
		["loop", "", "", 2.45],
		["close", BOOK, "Đồng hồ chỉ chiếu lại chuyện hôm ấy.", 3.15],
		["core", GIRL, "Tôi biết đường xuống rồi. Còn đường lên thì sao?", 3.7],
		["watch", BOOK, "Đồng hồ chạy lại rồi. Cổng phía đông nam dẫn tới tháp Không Gian.", 4.6],
	],
	"space_arrival": [
		["dock", GIRL, "Dấu giày của tôi… Sao lại ở bên kia cầu?", 3.2],
		["fold", BOOK, "Nhìn kìa. Hai đầu cầu đang chạm nhau.", 3.1],
		["knocks", GIRL, "Ba tiếng gõ. Giống hệt dưới hầm.", 3.1],
		["king", BOOK, "Astral gõ như thế để báo người cuối cùng đã qua cổng.", 4.2],
		["king", GIRL, "Vậy ai đón ông ấy ở bên này?", 2.85],
	],
	"space_farewell": [
		["ashes", GIRL, "Astral? Ông nghe thấy tôi không?", 2.9],
		["king", BOOK, "Nhìn kìa. Ông ấy tự bước ra khỏi áo choàng rồi.", 3.55],
		["knocks", BOOK, "Một… hai… ba. Người cuối cùng đã qua cổng.", 3.8],
		["knocks", GIRL, "Lần này là chính ông ấy.", 2.7],
		["page", GIRL, "Dưới vết mứt có một vòng chì. Đây là đường về à?", 3.7],
		["page", BOOK, "Chỉ nối được những nơi mình từng đặt chân. Chọn một trụ đã ghé để trở về.", 5.45],
		["page", GIRL, "Trong rừng chẳng có trụ nào… Về Garden thôi.", 3.55],
	],
	"orbit_arrival": [
		["lift", GIRL, "Cậu thấy không? Hòn đá đang rơi lên trời!", 3.35],
		["bearers", BOOK, "Bốn người nhận thần lực để đẩy lùi Incursion.", 4.95],
		["bearers", GIRL, "Cả Chronos và Astral… từng là người như tôi à?", 3.6],
		["orbit", BOOK, "Ừ. Họ sống mãi. Qua nghìn năm, họ vẫn mắc kẹt trong ngày hôm ấy.", 5.05],
		["orbit", BOOK, "Người giữ tháp này đã đỡ cả khu phố bằng hai tay.", 3.65],
		["orbit", GIRL, "Thế sao bây giờ ông ấy vẫn chưa đặt nó xuống?", 3.65],
		["wall", BOOK, "Đi hỏi ông ấy nhé. Bám theo cầu, dù cả thế giới có nghiêng đi.", 4.4],
	],
	"orbit_intro": [
		["chalk", "Orbit", "Đứng sau vạch phấn. Ở đây chưa từng mất một đứa trẻ nào.", 4.15],
		["hold", GIRL, "Ông giữ họ ở đây bao lâu rồi?", 2.85],
		["hold", "Orbit", "Đến khi hết rung.", 2.55],
		["tremor", BOOK, "Đất ngừng rung lâu rồi. Tay ông vẫn còn run.", 3.95],
	],
	"orbit_ending": [
		["bell", "", "", 2.35],
		["open_hand", "Orbit", "Cuối cùng… ta nghe thấy tiếng chuông rồi.", 3.55],
		["open_hand", GIRL, "Ông cứ buông tay. Tôi giữ mẩu phấn cho.", 3.35],
		["relief", GIRL, "Bốn người nhận thần lực… Còn người cầm sách kia là cậu à?", 4.45],
		["promise", BOOK, "Ừ. Tôi đã bảo họ cứ ký đi. Tôi sẽ đưa họ về.", 4.15],
		["promise", GIRL, "Vậy chúng ta quay lại đón họ đi.", 3.05],
		["return", BOOK, "Về Garden trước nhé. Tôi có chuyện phải kể với cậu.", 4.1],
	],
}
