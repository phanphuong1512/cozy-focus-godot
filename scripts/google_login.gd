class_name GoogleLogin
extends Node
## Nhận kết quả đăng nhập Google ngay trên máy người chơi (http://127.0.0.1:PORT/), rồi chuyển cho máy chủ xác thực.
## Trình duyệt không mở trang nào của máy chủ: Safe Browsing từng gắn cờ trang nhận token ở đó là nguy hiểm.

signal finished(user: Dictionary, error: String)

## Phải trùng Authorized redirect URI của OAuth client: http://127.0.0.1:38417/
const PORT := 38417
const MAX_REQUEST := 16384
const PAGE := """<!DOCTYPE html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Cozy Focus Room</title>
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;font:18px/1.5 Nunito,system-ui,sans-serif;background:#1b130f;color:#f7ebd9;text-align:center}h1{font-size:30px;margin:0 0 6px}p{margin:0;color:#cfb89e}</style></head>
<body><main role="status"><h1 id="t">Đang quay lại game...</h1><p id="d"></p></main><script>
const q=location.hash.slice(1);history.replaceState(null,'','/');
const show=(t,d)=>{document.getElementById('t').textContent=t;document.getElementById('d').textContent=d};
if(q)fetch('/token',{method:'POST',body:q}).then(r=>{if(!r.ok)throw 0;show('Xong rồi!','Đóng tab này và quay lại Cozy Focus Room.')}).catch(()=>show('Chưa đăng nhập được','Quay lại game và bấm đăng nhập lần nữa.'));
else show('Không có gì ở đây','Hãy bấm đăng nhập trong game.');
</script></body></html>"""

var _server := TCPServer.new()
var _conns: Array = [] # [StreamPeerTCP, PackedByteArray]
var _http := HTTPRequest.new()
var _state := ""


func _ready() -> void:
	_http.max_redirects = 0
	add_child(_http)
	set_process(false)


## false nếu cổng đang bận.
func start(state: String) -> bool:
	stop()
	if _server.listen(PORT, "127.0.0.1") != OK:
		return false
	_state = state
	set_process(true)
	return true


func stop() -> void:
	_state = ""
	_http.cancel_request()
	_server.stop()
	_conns.clear()
	set_process(false)


func auth_url() -> String:
	return "https://accounts.google.com/o/oauth2/v2/auth?" + HTTPClient.new().query_string_from_dict({
		"client_id": GameData.GOOGLE_CLIENT_ID,
		"redirect_uri": "http://127.0.0.1:%d/" % PORT,
		"response_type": "token",
		"scope": "openid email profile",
		"state": _state,
		"prompt": "select_account",
	})


func _process(_dt: float) -> void:
	while _server.is_connection_available():
		_conns.append([_server.take_connection(), PackedByteArray()])
	for c in _conns.duplicate():
		var peer: StreamPeerTCP = c[0]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_conns.erase(c)
			continue
		var n := peer.get_available_bytes()
		if n > 0:
			c[1] += peer.get_data(n)[1]
		var body: Variant = _request_body(c[1])
		if body == null and c[1].size() < MAX_REQUEST:
			continue
		_conns.erase(c)
		_answer(peer, c[1].get_string_from_utf8().get_slice("\r\n", 0), str(body))


## null khi trình duyệt chưa gửi hết.
func _request_body(buf: PackedByteArray) -> Variant:
	var text := buf.get_string_from_ascii()
	var head_end := text.find("\r\n\r\n")
	if head_end < 0:
		return null
	var length := 0
	for line in text.left(head_end).split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			length = line.get_slice(":", 1).to_int()
	var body := text.substr(head_end + 4)
	return body if body.length() >= length else null


func _answer(peer: StreamPeerTCP, request_line: String, body: String) -> void:
	var status := "200 OK"
	var token := ""
	var cancelled := false
	if request_line.begins_with("POST /token "):
		var form := {}
		for pair in body.split("&"):
			form[pair.get_slice("=", 0)] = pair.get_slice("=", 1).uri_decode()
		# state khớp mới là phiên do game này mở
		if _state.is_empty() or form.get("state", "") != _state:
			status = "400 Bad Request"
		else:
			token = str(form.get("access_token", ""))
			cancelled = token.is_empty()
	var page := PAGE.to_utf8_buffer()
	peer.put_data(("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [status, page.size()]).to_utf8_buffer())
	peer.put_data(page)
	if cancelled:
		_finish({}, "Bạn đã hủy đăng nhập Google.")
	elif not token.is_empty():
		_exchange(token)


## Dùng đúng các đường dẫn máy chủ đã có: mở phiên, gửi token, lấy tài khoản.
func _exchange(token: String) -> void:
	var state := _state
	var base := GameData.SERVER_URL
	var q := "?state=" + state.uri_encode()
	await _call(base + "/auth/google/start" + q)
	if _state != state:
		return
	await _call(base + "/api/auth/google/complete", JSON.stringify({"state": state, "access_token": token}))
	if _state != state:
		return
	var res := await _call(base + "/api/auth/google/status" + q)
	if _state != state:
		return
	if res.get("status") == "success" and res.get("user") is Dictionary:
		_finish(res["user"], "")
	else:
		_finish({}, str(res.get("error", "Chưa kết nối được máy chủ. Hãy thử đăng nhập lại.")))


func _call(url: String, post := "") -> Dictionary:
	var err := _http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_GET if post.is_empty() else HTTPClient.METHOD_POST, post)
	if err != OK:
		return {}
	var r: Array = await _http.request_completed
	var data: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[3].size() > 0 else null
	return data if data is Dictionary else {}


func _finish(user: Dictionary, error: String) -> void:
	# để trình duyệt nhận xong trang rồi mới đóng cổng
	_state = ""
	finished.emit(user, error)
	get_tree().create_timer(1.0).timeout.connect(func():
		if _state.is_empty():
			stop()
	)
