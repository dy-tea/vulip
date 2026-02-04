module zulip

import net.http
import encoding.base64
import x.json2

pub struct Client {
pub:
	email   string
	api_key string
	site    string // e.g. "https://chat.zulip.org"
	client  string // user agent string, similar to "VZulip/0.1"
}

pub struct SendMsgRequest {
pub:
	rtyp    StreamType @[json: 'type']
	to      json2.Any // stream id or list of emails
	topic   string    // for stream messages
	content string
}

pub struct GetMsgResponse {
pub:
	result      string
	msg         string
	message     Message
	raw_content string
}

pub struct ApiError {
pub:
	code   string
	msg    string
	result string
}

pub type ApiResult = json2.Any

fn (c &Client) auth_header() string {
	token := '${c.email}:${c.api_key}'
	encoded := base64.encode(token.bytes())
	return 'Basic ${encoded}'
}

fn (c &Client) do_post(path string, body map[string]string) !ApiResult {
	url := '${c.site}${path}'
	mut req := http.new_request(http.Method.post, url, '')
	req.header.set(.authorization, c.auth_header())
	req.header.set(.content_type, 'application/x-www-form-urlencoded')
	req.data = http.url_encode_form_data(body)

	resp := req.do() or { return error('http error: ${err.msg()}') }
	if resp.status_code !in [200, 201] {
		j := json2.decode[json2.Any](resp.body) or { 'N/A' }.as_map()['msg'] or { 'N/A' }.str()
		return error('zulip http status ${resp.status_code}, api error `${j}`')
	}
	return json2.decode[json2.Any](resp.body) or { return error('json decode error: ${err.msg()}') }
}

fn (c &Client) do_get(path string, body map[string]string) !ApiResult {
	url := '${c.site}${path}'
	mut req := http.new_request(http.Method.get, url, '')
	req.header.set(.authorization, c.auth_header())
	req.data = http.url_encode_form_data(body)

	resp := req.do() or { return error('http error: ${err.msg()}') }
	if resp.status_code !in [200, 201] {
		j := json2.decode[json2.Any](resp.body) or { 'N/A' }.as_map()['msg'] or { 'N/A' }.str()
		return error('zulip http status ${resp.status_code}, api error `${j}`')
	}
	return json2.decode[json2.Any](resp.body) or { return error('json decode error: ${err.msg()}') }
}

pub fn Client.new(email string, api_key string, site string, client_name string) !Client {
	if email.len == 0 || api_key.len == 0 || site.len == 0 {
		return error('email, api_key, and site must be non-empty')
	}
	return Client{
		email:   email
		api_key: api_key
		site:    site.trim_right('/')
		client:  if client_name.len == 0 { 'VZulip/0.1' } else { client_name }
	}
}

pub fn (c &Client) send_message(req SendMsgRequest) !ApiResult {
	mut body := {
		'type':    req.rtyp.str()
		'content': req.content
	}

	if req.rtyp == .stream {
		body['to'] = req.to.str()
		body['topic'] = req.topic
	} else {
		body['to'] = req.to.json_str()
	}

	return c.do_post('/api/v1/messages', body)
}

pub fn (c &Client) get_raw_message(id int) !GetMsgResponse {
	res := c.do_get('/api/v1/messages/${id}', {})!
	return json2.decode[GetMsgResponse](res.str())
}
